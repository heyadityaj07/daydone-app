import 'package:day_done/widgets/skeleton.dart';
import 'package:day_done/widgets/motion.dart';
import 'package:day_done/configure/payment_status_color.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/employees_controller.dart';
import 'package:day_done/controller/interactive_tour_controller.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/controller/owner/job/myjobs_controller.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/xero_sync_state.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/job/screen/my_jobs_screen.dart';
import 'package:day_done/views/job/widget/add_site_visit_sheet.dart';
import 'package:day_done/views/job/widget/create_job_card_dialog.dart';
import 'package:day_done/widget/key_board_disable.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../configure/color.dart';
import '../../../controller/owner/job/jobs_controller.dart';
import '../../../offlinedata/sharepreferencedata.dart';

class JobsScreen extends GetView<JobsController> {
  JobsScreen({super.key});

  final RxString selectedView = "All Jobs".obs;
  final RxBool isAddMenuOpen = false.obs;
  static DateTime? _lastAddJobTap;

  void _handleAddJobTap(BuildContext context) {
    final now = DateTime.now();
    if (_lastAddJobTap != null &&
        now.difference(_lastAddJobTap ?? now) < const Duration(seconds: 1)) {
      return;
    }
    _lastAddJobTap = now;

    Get.delete<AddJobController>();
    Get.put(AddJobController());
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => CreateJobCardDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return KeyBoardDisable(
      child: Obx(() {
        final isDeleting = controller.isDeleting.value;
        return AbsorbPointer(
          absorbing: isDeleting,
          child: Scaffold(
            backgroundColor: theme.MprimaryBackground,
            appBar: PreferredSize(
              preferredSize: const Size.fromHeight(kToolbarHeight),
              child: Obx(() {
                return AppBar(
                  backgroundColor: theme.MprimaryBackground,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  centerTitle: false,
                  titleSpacing: 16,
                  title: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedView.value,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: theme.MprimaryText,
                      ),
                      selectedItemBuilder: (BuildContext context) {
                        return ["My Jobs", "All Jobs"].map<Widget>((
                          String item,
                        ) {
                          return Container(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              "Jobs",
                              style: outfitMedium(
                                fontSize: 17,
                                color: theme.MprimaryText,
                              ),
                            ),
                          );
                        }).toList();
                      },
                      dropdownColor: theme.McardBackground,
                      borderRadius: BorderRadius.circular(12),
                      items: ["My Jobs", "All Jobs"].map((view) {
                        bool isSelected = selectedView.value == view;
                        return DropdownMenuItem(
                          value: view,
                          child: Text(
                            view,
                            style: outfitMedium(
                              fontSize: 17,
                              color: isSelected
                                  ? theme.linkColor
                                  : theme.MprimaryText,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          selectedView.value = val;
                        }
                      },
                    ),
                  ),
                  actions: [
                    if (selectedView.value != "My Jobs")
                      Padding(
                        padding: const EdgeInsets.only(
                          right: 16,
                          bottom: 8,
                          left: 16,
                          top: 8,
                        ),
                        child: Row(
                          children: [
                            Obx(() {
                              final unsyncedCount =
                                  controller.unsyncedCompletedJobs.length;
                              if (controller.isAccountingConnected &&
                                  unsyncedCount > 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: controller.handleBulkSync,
                                    child: Container(
                                      height: 40,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        color: const Color(
                                          0xFF9333EA,
                                        ), // purple-600
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.cloud_upload_outlined,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            "Bulk Sync ($unsyncedCount)",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w500,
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
                            const SizedBox(width: 8),
                            PopupMenuButton<String>(
                              tooltip: '',
                              elevation: 6,
                              shadowColor: Colors.black.withValues(alpha: 0.12),
                              surfaceTintColor: Colors.transparent,
                              position: PopupMenuPosition.under,
                              offset: const Offset(0, 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: theme.isDarkMode
                                      ? theme.MstrokeColor
                                      : const Color(0xFFF1F5F9),
                                  width: 1,
                                ),
                              ),
                              color: theme.isDarkMode
                                  ? theme.McardBackground
                                  : Colors.white,
                              constraints: const BoxConstraints(
                                minWidth: 180,
                                maxWidth: 210,
                              ),
                              padding: EdgeInsets.zero,
                              onOpened: () => isAddMenuOpen.value = true,
                              onCanceled: () => isAddMenuOpen.value = false,
                              onSelected: (val) {
                                isAddMenuOpen.value = false;
                                if (val == 'job') {
                                  _handleAddJobTap(context);
                                } else if (val == 'site_visit') {
                                  showAddSiteVisitBottomSheet(context);
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem<String>(
                                  value: 'job',
                                  height: 46,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDCFCE7),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: const Color(
                                              0xFF86EFAC,
                                            ).withValues(alpha: 0.6),
                                            width: 1,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.work_outline_rounded,
                                          color: Color(0xFF16A34A),
                                          size: 17,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        "Add Job",
                                        style: outfitMedium(
                                          fontSize: 14,
                                          color: theme.MprimaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'site_visit',
                                  height: 46,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3E8FF),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: const Color(
                                              0xFFD8B4FE,
                                            ).withValues(alpha: 0.6),
                                            width: 1,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.content_paste_outlined,
                                          color: Color(0xFF9333EA),
                                          size: 17,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        "Add Site Visit",
                                        style: outfitMedium(
                                          fontSize: 14,
                                          color: theme.MprimaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              child: Obx(() {
                                final isOpen = isAddMenuOpen.value;
                                return Container(
                                  key:
                                      (Get.isRegistered<
                                        InteractiveTourController
                                      >())
                                      ? InteractiveTourController
                                            .to
                                            .homeAddJobKey
                                      : null,
                                  height: 40,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    color: const Color(0xFF00A651),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.add,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 4),
                                      const Text(
                                        "Add",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        isOpen
                                            ? Icons.keyboard_arrow_up_rounded
                                            : Icons.keyboard_arrow_down_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              }),
            ),
            body: Obx(() {
              if (selectedView.value == "My Jobs") {
                if (!Get.isRegistered<MyJobsController>()) {
                  Get.put(MyJobsController());
                }
                return const MyJobsView();
              }
              return Column(
                children: revealAll([
                  /// SEARCH
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: theme.MstrokeColor, width: 1),
                      ),
                      child: TextField(
                        controller: controller.searchController,
                        onChanged: (value) {
                          controller.searchText.value = value;
                        },
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          border: InputBorder.none,
                          hintText: "Search by job ID, customer, or title",
                          hintStyle: const TextStyle(
                            color: Color(0xFF9AA3AF),
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            size: 20,
                            color: Color(0xFF9AA3AF),
                          ),
                          suffixIcon: Obx(
                            () => controller.searchText.value.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      size: 18,
                                      color: Color(0xFF9AA3AF),
                                    ),
                                    onPressed: controller.clearSearch,
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  Obx(
                    () => Align(
                      alignment: Alignment.centerLeft,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FilterChipWidget(
                              label: "All",
                              selected:
                                  controller.selectedFilter.value == "All",
                              onTap: () =>
                                  controller.selectedFilter.value = "All",
                            ),
                            FilterChipWidget(
                              label: "Recently Added",
                              selected:
                                  controller.selectedFilter.value ==
                                  "Recently Added",
                              onTap: () => controller.selectedFilter.value =
                                  "Recently Added",
                            ),
                            // FilterChipWidget(
                            //   label: "Waiting",
                            //   selected:
                            //       controller.selectedFilter.value == "Waiting",
                            //   onTap: () =>
                            //       controller.selectedFilter.value = "Waiting",
                            // ),
                            FilterChipWidget(
                              label: "Scheduled",
                              selected:
                                  controller.selectedFilter.value ==
                                  "Scheduled",
                              onTap: () =>
                                  controller.selectedFilter.value = "Scheduled",
                            ),
                            FilterChipWidget(
                              label: "Completed",
                              selected:
                                  controller.selectedFilter.value ==
                                  "Completed",
                              onTap: () =>
                                  controller.selectedFilter.value = "Completed",
                            ),
                            FilterChipWidget(
                              label: "Unpaid",
                              selected:
                                  controller.selectedFilter.value == "Unpaid",
                              onTap: () =>
                                  controller.selectedFilter.value = "Unpaid",
                            ),
                            FilterChipWidget(
                              label: "Site Visits",
                              selected:
                                  controller.selectedFilter.value ==
                                  "Site Visits",
                              onTap: () => controller.selectedFilter.value =
                                  "Site Visits",
                            ),
                            if (controller.hasDraftJobs)
                              FilterChipWidget(
                                label: "Drafts",
                                selected:
                                    controller.selectedFilter.value == "Drafts",
                                onTap: () =>
                                    controller.selectedFilter.value = "Drafts",
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  /// FILTERS & SORT
                  const JobFilterBar(),

                  const SizedBox(height: 4),

                  /// JOB LIST
                  Expanded(
                    child: Obx(() {
                      if (controller.isLoading.value) {
                        return const JobListSkeleton();
                      }

                      if (controller.filteredJobs.isEmpty) {
                        return const EmptyState(
                          icon: Icons.work_off_outlined,
                          message: "No jobs found",
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.only(
                          left: 20,
                          right: 20,
                          top: 10,
                          bottom: 100,
                        ),
                        itemCount: controller.filteredJobs.length,
                        itemBuilder: (context, index) {
                          final job = controller.filteredJobs[index];
                          if (controller.selectedFilter.value == "Drafts") {
                            return revealListItem(index, DraftCard(draft: job));
                          }
                          return revealListItem(index, JobCard(job: job));
                        },
                      );
                    }),
                  ),
                ], keepTail: 1),
              );
            }),
          ),
        );
      }),
    );
  }
}

class FilterChipWidget extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const FilterChipWidget({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? secondryprimary
                  : theme.MsecondaryText, // from your color file
              width: 1,
            ),
          ),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 180),
            style: TextStyle(
              color: selected ? inverseText : theme.MsecondaryText,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}

String _formatMonthDisplay(String monthYear) {
  if (monthYear == "All") return "All Months";
  try {
    final parts = monthYear.split('-');
    final year = parts[0];
    final month = int.parse(parts[parts.length - 1]);
    final monthName = [
      "",
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ][month];
    return "$monthName $year";
  } catch (e) {
    return monthYear;
  }
}

String _dateRangeLabel(DateTime? start, DateTime? end) {
  final format = DateFormat('dd/MM');
  if (start != null && end != null) {
    return "${format.format(start)} - ${format.format(end)}";
  }
  if (start != null) return "From ${format.format(start)}";
  if (end != null) return "Up to ${format.format(end)}";
  return "All Dates";
}

String _assignedLabel(String id) {
  if (id == 'unassigned') return 'Unassigned';
  final empCtrl = Get.find<EmployeesController>();
  final emp = empCtrl.employees.firstWhereOrNull((e) => e.id == id);
  return emp?.fullName ?? emp?.name ?? 'Assigned To';
}

String _assignedSelectionLabel(List<String> ids) {
  if (ids.isEmpty) return "Assigned To";
  return ids.length == 1 ? _assignedLabel(ids.first) : "${ids.length} selected";
}

/// Filters button and sort menu, followed by removable chips for whatever is
/// currently applied.
class JobFilterBar extends StatelessWidget {
  const JobFilterBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<JobsController>();

    // Registered here so it lives with the screen, not with the filter sheet.
    if (!Get.isRegistered<EmployeesController>()) {
      Get.put(EmployeesController());
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Obx(() {
        final chips = _activeChips(controller);
        // Drafts and Recently Added keep their own order.
        final canSort =
            controller.selectedFilter.value != "Drafts" &&
            controller.selectedFilter.value != "Recently Added";

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const _JobFilterSheet(),
                  ),
                  child: _FilterPill(
                    icon: Icons.tune_rounded,
                    label: "Filters",
                    count: chips.length,
                  ),
                ),
                if (canSort) ...[
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    tooltip: 'Sort jobs',
                    initialValue: controller.jobSort.value,
                    position: PopupMenuPosition.under,
                    color: theme.McardBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (val) => controller.jobSort.value = val,
                    itemBuilder: (_) => const {'az': 'A–Z', 'date': 'Date'}
                        .entries
                        .map(
                          (e) => PopupMenuItem<String>(
                            value: e.key,
                            child: Text(
                              e.value,
                              style: outfitMedium(
                                fontSize: 14,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    child: _FilterPill(
                      icon: Icons.swap_vert_rounded,
                      label: controller.jobSort.value == 'az' ? 'A–Z' : 'Date',
                    ),
                  ),
                ],
              ],
            ),
            if (chips.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ...chips.map(
                      (chip) => InputChip(
                        label: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 160),
                          child: Text(
                            chip.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        labelStyle: outfitMedium(
                          fontSize: 12,
                          color: theme.MprimaryText,
                        ),
                        backgroundColor: primary.withValues(alpha: 0.08),
                        side: BorderSide(color: primary.withValues(alpha: 0.4)),
                        shape: const StadiumBorder(),
                        deleteIcon: const Icon(Icons.close_rounded, size: 16),
                        deleteIconColor: theme.MsecondaryText,
                        onDeleted: chip.onRemove,
                      ),
                    ),
                    TextButton(
                      onPressed: controller.clearFilters,
                      child: Text(
                        "Clear all",
                        style: outfitMedium(fontSize: 12, color: primary),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }

  List<({String label, VoidCallback onRemove})> _activeChips(
    JobsController controller,
  ) {
    final customerId = controller.selectedCustomer.value;
    final month = controller.selectedMonth.value;
    final start = controller.filterStartDate.value;
    final end = controller.filterEndDate.value;
    final assigned = controller.selectedAssignedEmployees.toList();

    return [
      if (customerId != "All")
        (
          label:
              controller.customerModels
                  .firstWhereOrNull((c) => c.id == customerId)
                  ?.name ??
              "Customer",
          onRemove: () => controller.selectedCustomer.value = "All",
        ),
      if (month != "All")
        (
          label: _formatMonthDisplay(month),
          onRemove: () => controller.selectedMonth.value = "All",
        ),
      if (start != null || end != null)
        (
          label: _dateRangeLabel(start, end),
          onRemove: () {
            controller.filterStartDate.value = null;
            controller.filterEndDate.value = null;
          },
        ),
      if (assigned.isNotEmpty)
        (
          label: _assignedSelectionLabel(assigned),
          onRemove: () => controller.selectedAssignedEmployees.clear(),
        ),
      if (controller.hideRecurring.value)
        (
          label: "Recurring hidden",
          onRemove: () => controller.hideRecurring.value = false,
        ),
    ];
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.icon, required this.label, this.count = 0});

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final active = count > 0;

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? primary : theme.MstrokeColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: active ? primary : theme.MsecondaryText),
          const SizedBox(width: 6),
          Text(
            label,
            style: outfitMedium(fontSize: 13, color: theme.MprimaryText),
          ),
          if (active) ...[
            const SizedBox(width: 6),
            CircleAvatar(
              radius: 9,
              backgroundColor: primary,
              child: Text(
                "$count",
                style: outfitMedium(fontSize: 11, color: Colors.white),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _JobFilterSheet extends StatelessWidget {
  const _JobFilterSheet();

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<JobsController>();

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: outfitMedium(fontSize: 13, color: theme.MsecondaryText),
      ),
    );

    Widget field(Widget dropdown) => Container(
      height: 50,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: DropdownButtonHideUnderline(child: dropdown),
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: theme.MprimaryBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Filters",
                      style: outfitMedium(
                        fontSize: 17,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.clearFilters,
                    child: Text(
                      "Clear all",
                      style: outfitMedium(fontSize: 13, color: primary),
                    ),
                  ),
                ],
              ),
              heading("Customer"),
              Obx(
                () => field(
                  DropdownButton<String>(
                    isExpanded: true,
                    dropdownColor: theme.McardBackground,
                    value: controller.selectedCustomer.value,
                    items: [
                      DropdownMenuItem<String>(
                        value: "All",
                        child: Text(
                          "All Customers",
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ...controller.customerModels.map(
                        (c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text(
                            c.name,
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.MprimaryText,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        controller.selectedCustomer.value = val;
                      }
                    },
                  ),
                ),
              ),
              heading("Month"),
              Obx(
                () => field(
                  DropdownButton<String>(
                    isExpanded: true,
                    dropdownColor: theme.McardBackground,
                    value: controller.selectedMonth.value,
                    items: ["All", ...controller.availableMonths]
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(
                              _formatMonthDisplay(m),
                              style: outfitMedium(
                                fontSize: 13,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        controller.selectedMonth.value = val;
                      }
                    },
                  ),
                ),
              ),
              heading("Date range"),
              const _DateRangeFilterDropdown(),
              heading("Assigned to"),
              const _AssignedToFilterDropdown(),
              const SizedBox(height: 8),
              Obx(
                () => Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Hide recurring jobs",
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ),
                    Switch(
                      value: controller.hideRecurring.value,
                      onChanged: (val) => controller.hideRecurring.value = val,
                      activeThumbColor: primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    "Show results",
                    style: outfitMedium(fontSize: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateRangeFilterDropdown extends StatelessWidget {
  const _DateRangeFilterDropdown();

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final jobsCtrl = Get.find<JobsController>();

    return Obx(() {
      final start = jobsCtrl.filterStartDate.value;
      final end = jobsCtrl.filterEndDate.value;

      final label = _dateRangeLabel(start, end);

      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _DateRangeFilterSheet(),
        ),
        child: Container(
          height: 46,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: outfitMedium(fontSize: 13, color: theme.MprimaryText),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down,
                color: theme.MsecondaryText,
                size: 20,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _DateRangeFilterSheet extends StatefulWidget {
  const _DateRangeFilterSheet();

  @override
  State<_DateRangeFilterSheet> createState() => _DateRangeFilterSheetState();
}

class _DateRangeFilterSheetState extends State<_DateRangeFilterSheet> {
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    final ctrl = Get.find<JobsController>();
    _startDate = ctrl.filterStartDate.value;
    _endDate = ctrl.filterEndDate.value;
  }

  void _applyFilter() {
    final ctrl = Get.find<JobsController>();
    ctrl.filterStartDate.value = _startDate;
    ctrl.filterEndDate.value = _endDate;
    Get.back();
  }

  void _clearFilter() {
    setState(() {
      _startDate = null;
      _endDate = null;
    });
  }

  Future<void> _pickDate(bool isStart) async {
    final initialDate = isStart
        ? (_startDate ?? DateTime.now())
        : (_endDate ?? _startDate ?? DateTime.now());

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: colorPrimary, // header background color
              onPrimary: Colors.white, // header text color
              onSurface: ThemeConfig(context).MprimaryText, // body text color
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Custom Date Range",
                style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
              ),
              IconButton(
                onPressed: () => Get.back(),
                icon: Icon(Icons.close, color: theme.MsecondaryText),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Text(
            "FROM",
            style: outfitMedium(fontSize: 12, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _pickDate(true),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: theme.MstrokeColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 18,
                    color: theme.MsecondaryText,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _startDate == null
                          ? "Start date"
                          : DateFormat('dd/MM/yyyy').format(_startDate!),
                      style: outfitRegular(
                        fontSize: 14,
                        color: _startDate == null
                            ? theme.MsecondaryText
                            : theme.MprimaryText,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down,
                    size: 20,
                    color: theme.MsecondaryText,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          Text(
            "TO",
            style: outfitMedium(fontSize: 12, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => _pickDate(false),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: theme.MstrokeColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 18,
                    color: theme.MsecondaryText,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _endDate == null
                          ? "End date"
                          : DateFormat('dd/MM/yyyy').format(_endDate!),
                      style: outfitRegular(
                        fontSize: 14,
                        color: _endDate == null
                            ? theme.MsecondaryText
                            : theme.MprimaryText,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down,
                    size: 20,
                    color: theme.MsecondaryText,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 30),

          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: _clearFilter,
                  style: TextButton.styleFrom(
                    backgroundColor: theme.McardBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: theme.MstrokeColor),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    "Clear",
                    style: outfitMedium(
                      fontSize: 16,
                      color: theme.MprimaryText,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextButton(
                  onPressed: _applyFilter,
                  style: TextButton.styleFrom(
                    backgroundColor: colorPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: Text(
                    "Apply",
                    style: outfitMedium(fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom + 20),
        ],
      ),
    );
  }
}

class _AssignedToFilterDropdown extends StatelessWidget {
  const _AssignedToFilterDropdown();

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final jobsCtrl = Get.find<JobsController>();

    if (!Get.isRegistered<EmployeesController>()) {
      Get.put(EmployeesController());
    }

    return Obx(() {
      final label = _assignedSelectionLabel(jobsCtrl.selectedAssignedEmployees);

      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _AssignedToFilterSheet(),
        ),
        child: Container(
          height: 46,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: outfitMedium(fontSize: 13, color: theme.MprimaryText),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: theme.MsecondaryText,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _AssignedToFilterSheet extends StatefulWidget {
  const _AssignedToFilterSheet();

  @override
  State<_AssignedToFilterSheet> createState() => _AssignedToFilterSheetState();
}

class _AssignedToFilterSheetState extends State<_AssignedToFilterSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  final RxList<String> _tempSelected = <String>[].obs;

  @override
  void initState() {
    super.initState();
    _tempSelected.assignAll(
      Get.find<JobsController>().selectedAssignedEmployees,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final jobsCtrl = Get.find<JobsController>();
    final empCtrl = Get.find<EmployeesController>();

    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.9,
      expand: false,
      builder: (_, scrollController) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.MstrokeColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Assigned To",
                    style: outfitMedium(
                      fontSize: 18,
                      color: theme.MprimaryText,
                    ),
                  ),
                ),
                Obx(
                  () => TextButton(
                    onPressed: _tempSelected.isEmpty
                        ? null
                        : () => _tempSelected.clear(),
                    child: const Text("Clear"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() {
                _query = value.trim().toLowerCase();
              }),
              decoration: InputDecoration(
                hintText: "Search team members...",
                prefixIcon: Icon(
                  Icons.search,
                  size: 20,
                  color: theme.MsecondaryText,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: primary),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Obx(() {
                final employees = empCtrl.employees
                    .where((emp) => emp.assignable)
                    .where((emp) {
                      if (_query.isEmpty) return true;
                      return emp.fullName.toLowerCase().contains(_query) ||
                          emp.name.toLowerCase().contains(_query) ||
                          emp.email.toLowerCase().contains(_query);
                    })
                    .toList();

                return ListView(
                  controller: scrollController,
                  children: [
                    _AssignedFilterTile(
                      id: 'unassigned',
                      title: 'Unassigned',
                      italic: true,
                      selectedIds: _tempSelected,
                    ),
                    ...employees.map(
                      (emp) => _AssignedFilterTile(
                        id: emp.id,
                        title: emp.fullName.isNotEmpty
                            ? emp.fullName
                            : emp.name,
                        selectedIds: _tempSelected,
                      ),
                    ),
                  ],
                );
              }),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  jobsCtrl.selectedAssignedEmployees.assignAll(_tempSelected);
                  Get.back();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Apply Filters',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignedFilterTile extends StatelessWidget {
  final String id;
  final String title;
  final bool italic;
  final RxList<String> selectedIds;

  const _AssignedFilterTile({
    required this.id,
    required this.title,
    required this.selectedIds,
    this.italic = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      final isSelected = selectedIds.contains(id);
      return CheckboxListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        value: isSelected,
        activeColor: primary,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            color: theme.MprimaryText,
          ),
        ),
        onChanged: (checked) {
          if (checked == true) {
            if (!selectedIds.contains(id)) selectedIds.add(id);
          } else {
            selectedIds.remove(id);
          }
        },
      );
    });
  }
}

class JobCard extends StatelessWidget {
  final HomeJobModel job;

  const JobCard({super.key, required this.job});

  String _formatDate(DateTime? date) {
    if (date == null || (job.noDateRequired && !job.isSiteVisit)) {
      return 'No Date - No Time';
    }
    final dateStr = DateFormat('dd/MM/yyyy').format(date);
    if (job.isSiteVisit &&
        (date.hour != 0 || date.minute != 0 || date.second != 0)) {
      return '$dateStr - ${DateFormat('hh:mm a').format(date)}';
    }
    if (job.noTimeRequired) {
      return job.isSiteVisit ? '$dateStr - Any time' : '$dateStr - No Time';
    }
    if (date.hour == 0 && date.minute == 0) {
      return dateStr;
    }
    final timeStr = DateFormat('HH:mm').format(date);
    return "$dateStr at $timeStr";
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.isRegistered<JobsController>()
        ? Get.find<JobsController>()
        : Get.put(JobsController());

    /// Job status color
    Color statusColor;
    if (job.isSiteVisit) {
      statusColor = const Color(0xFF9333EA);
    } else if (job.status.toLowerCase() == 'in progress') {
      statusColor = warningColor;
    } else if (job.status.toLowerCase() == 'completed') {
      statusColor = successColor;
    } else if (job.status.toLowerCase() == 'waiting') {
      statusColor = Colors.yellow.shade700;
    } else if (job.status.toLowerCase() == 'rejected') {
      statusColor = errorColor;
    }
    // else if (job.status.toLowerCase() == 'confirmed') {
    //   statusColor = Colors.teal;
    // }
    else {
      statusColor = colorPrimary;
    }

    /// Payment color
    final Color paymentColor = paymentStatusColor(job.paymentStatus);

    final displayTitle = job.jobReference.isNotEmpty
        ? job.jobReference
        : (job.title.isNotEmpty ? job.title : 'Untitled Job');
    final secondaryTitle = (job.jobReference.isNotEmpty &&
            job.title.isNotEmpty &&
            job.title != job.jobReference &&
            !job.title.startsWith('SV-'))
        ? job.title
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: job.isSiteVisit
            ? const Color(0xFF9333EA).withValues(alpha: 0.02)
            : null,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: job.isSiteVisit
              ? const Color(0xFF9333EA).withValues(alpha: 0.3)
              : theme.MstrokeColor,
          width: 1,
        ),
        boxShadow: [
          if (!theme.isDarkMode)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// TITLE + STATUS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (secondaryTitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        secondaryTitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          job.isSiteVisit
                              ? "Site Visit"
                              : (job.status.capitalizeFirst ?? job.status),
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (AppPreferences.getRole() == 'owner' ||
                              AppPreferences.getRole() == 'manager')
                            GestureDetector(
                              onTap: () =>
                                  controller.deleteJob(job),
                              child: Icon(
                                Icons.delete_outline,
                                color: errorRed.withValues(alpha: 0.7),
                                size: 20,
                              ),
                            ),
                          if (job.isRecurring == true) ...[
                            const SizedBox(height: 12),
                            Icon(
                              Icons.sync,
                              size: 16,
                              color: job.status.toLowerCase() == 'scheduled'
                                  ? colorPrimary
                                  : Colors.yellow.shade700,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),

                  if (!job.isSiteVisit && controller.isAccountingConnected && job.syncToAccounting != false) ...[
                    const SizedBox(height: 6),
                    Obx(() {
                      final isSyncing = controller.syncingJobs.contains(job.id);
                      final invoice = controller.xeroInvoiceFor(job.id);

                      if (controller.isJobSynced(job)) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outline,
                                color: Colors.green,
                                size: 14,
                              ),
                              SizedBox(width: 4),
                              Text(
                                "Synced",
                                style: TextStyle(
                                  color: Colors.green,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      if (controller.canManuallySync(job)) {
                        // A synced invoice here means another one is not yet.
                        final state =
                            invoice == null ||
                                isVerifiedXeroInvoiceSync(invoice)
                            ? null
                            : deriveXeroSyncState(
                                isXeroConnected:
                                    controller.isAccountingConnected,
                                autoSync: controller.isXeroAutoSync,
                                invoice: invoice,
                              );
                        final color = state?.color ?? Colors.purple;
                        final label = isSyncing
                            ? "Syncing..."
                            : state?.label ?? "Sync";
                        final icon = state?.icon ?? Icons.cloud_upload_outlined;

                        return GestureDetector(
                          onTap: isSyncing
                              ? null
                              : () => controller.handleSyncToAccounting(job),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                isSyncing
                                    ? SizedBox(
                                        width: 10,
                                        height: 10,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: color,
                                        ),
                                      )
                                    : Icon(
                                        icon,
                                        color: color,
                                        size: 14,
                                      ),
                                const SizedBox(width: 4),
                                Text(
                                  label,
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    }),
                  ],
                ],
              ),
            ],
          ),

          /// SYNC FAILURE / ATTENTION BANNER
          if (!job.isSiteVisit && controller.isAccountingConnected && job.syncToAccounting != false)
            Obx(() {
              final isSyncing = controller.syncingJobs.contains(job.id);
              final isCompleted = job.status.toLowerCase() == 'completed';
              final invoice = controller.xeroInvoiceFor(job.id);

              String? errorMsg;
              bool showBanner = false;
              bool isExhausted = false;

              if (invoice != null) {
                final state = deriveXeroSyncState(
                  isXeroConnected: controller.isAccountingConnected,
                  autoSync: controller.isXeroAutoSync,
                  invoice: invoice,
                );
                if (state == XeroInvoiceSyncState.needsAttention ||
                    state == XeroInvoiceSyncState.retrying) {
                  showBanner = true;
                  errorMsg = invoice.accountingSync?.lastError;
                  isExhausted = recoverableInvoice([invoice]) != null;
                }
              } else {
                final isSynced = job.accountingSync?['synced'] == true;
                final hasError =
                    job.accountingSync?['syncError'] != null &&
                    job.accountingSync?['syncError'].toString().isNotEmpty == true;
                if (!isSynced && isCompleted && hasError) {
                  showBanner = true;
                  errorMsg = job.accountingSync?['syncError']?.toString();
                }
              }

              if (showBanner &&
                  controller.canManuallySync(job) &&
                  errorMsg != null &&
                  errorMsg.isNotEmpty) {
                return Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 4),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: (isExhausted ? Colors.amber : Colors.red).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (isExhausted ? Colors.amber : Colors.red).withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isExhausted ? Icons.warning_amber_rounded : Icons.error_outline,
                        color: isExhausted ? Colors.amber.shade800 : Colors.red,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isExhausted ? "Manual Investigation Required" : "Sync Failed",
                              style: TextStyle(
                                color: isExhausted ? Colors.amber.shade900 : Colors.red,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              errorMsg,
                              style: TextStyle(
                                color: isExhausted ? Colors.amber.shade900 : Colors.red,
                                fontSize: 11,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: isSyncing
                                  ? null
                                  : () => controller.handleSyncToAccounting(job),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.refresh,
                                    color: Colors.blue.shade700,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isExhausted ? "Resolve & Recover" : "Retry Sync",
                                    style: TextStyle(
                                      color: Colors.blue.shade700,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }),

          /// CLIENT
          Row(
            children: [
              const Icon(Icons.person_outline, size: 16, color: primary),
              const SizedBox(width: 8),
              Text(
                job.customerName,
                style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
              ),
            ],
          ),

          const SizedBox(height: 8),

          /// DATE
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: job.isSiteVisit ? const Color(0xFF9333EA) : primary,
              ),
              const SizedBox(width: 8),
              Text(
                _formatDate(job.effectiveScheduledDate),
                style: TextStyle(
                  fontSize: 12,
                  color: job.isSiteVisit
                      ? const Color(0xFF9333EA)
                      : theme.MsecondaryText,
                  fontWeight: job.isSiteVisit
                      ? FontWeight.w500
                      : FontWeight.normal,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          /// AMOUNT + PAYMENT STATUS / DRAFT QUOTE STATUS
          if (job.isSiteVisit)
            Row(
              children: [
                const Icon(
                  Icons.request_quote_outlined,
                  size: 16,
                  color: Color(0xFF9333EA),
                ),
                const SizedBox(width: 8),
                Text(
                  job.hasQuote
                      ? "Draft Quote £${job.calculateQuoteTotal().toStringAsFixed(2)}"
                      : "Total: No quote",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "Pending",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.orange.shade700,
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                const Icon(Icons.currency_pound, size: 16, color: primary),
                const SizedBox(width: 8),
                Text(
                  "£${job.calculateQuoteTotal().toStringAsFixed(2)}",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  job.displayPaymentStatus,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: paymentColor,
                  ),
                ),
              ],
            ),

          // Always show the Assigned row; display "Unassigned" when empty.
          ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.group_outlined, size: 16, color: primary),
                    const SizedBox(width: 8),
                    Text(
                      "Assigned: ",
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),

                (job.assignedEmployees ?? []).isEmpty
                    ? Text(
                        'Unassigned',
                        style: TextStyle(
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          color: theme.MsecondaryText,
                        ),
                      )
                    : Obx(() {
                        final empCtrl = Get.isRegistered<EmployeesController>()
                            ? Get.find<EmployeesController>()
                            : Get.put(EmployeesController());

                        final employeesList = empCtrl.employees.toList();

                        final avatars = job.assignedEmployees!
                            .map<Widget?>((empId) {
                              final emp = employeesList
                                  .where((e) => e.id == empId)
                                  .firstOrNull;

                              String? resolvedName;
                              if (emp != null) {
                                // Skip employees that are not assignable to jobs
                                if (!emp.assignable) return null;
                                resolvedName = emp.fullName.trim();
                              } else if (empId == AppPreferences.getUserId()) {
                                resolvedName = AppPreferences.getDisplayName()
                                    ?.trim();
                              }

                              if (resolvedName == null ||
                                  resolvedName.isEmpty) {
                                return null;
                              }

                              final String initials;
                              final parts = resolvedName.split(' ');
                              if (parts.length > 1 && parts[1].isNotEmpty) {
                                initials =
                                    parts[0][0].toUpperCase() +
                                    parts[1][0].toUpperCase();
                              } else {
                                initials = parts[0].length >= 2
                                    ? parts[0].substring(0, 2).toUpperCase()
                                    : parts[0].toUpperCase();
                              }

                              return CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.grey.shade200,
                                child: Text(
                                  initials,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              );
                            })
                            .whereType<Widget>()
                            .toList();

                        if (avatars.isEmpty) {
                          return Text(
                            'Unassigned',
                            style: TextStyle(
                              fontSize: 13,
                              fontStyle: FontStyle.italic,
                              color: theme.MsecondaryText,
                            ),
                          );
                        }

                        return Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: avatars,
                        );
                      }),
              ],
            ),
          ],

          if (!job.isSiteVisit && controller.isAccountingConnected) ...[
            const SizedBox(height: 14),

            /// SYNC TO ACCOUNTING TOGGLE (shown only when accounting is connected and not a site visit)
            Obx(() {
              final _ = controller.syncingJobs.length; // register Rx
              final syncOn = job.syncToAccounting != false;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.cloud_outlined,
                          size: 16,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Sync to Accounting:',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                    Switch(
                      value: syncOn,
                      onChanged: (val) =>
                          controller.toggleSyncToAccounting(job, val),
                      activeThumbColor: colorPrimary,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ],
                ),
              );
            }),
          ] else ...[
            const SizedBox(height: 14),
          ],

          /// VIEW DETAILS BUTTON
          Pressable(
            onTap: () {
              // Clear the search so the jobs list is fully restored on back
              if (Get.isRegistered<JobsController>()) {
                Get.find<JobsController>().clearSearch();
              }
              Get.toNamed(Routes.jobDetails, arguments: job.id);
            },

            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: job.isSiteVisit
                    ? const Color(0xFF9333EA).withValues(alpha: 0.08)
                    : theme.MsecondaryBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  job.isSiteVisit ? "View Site Visit" : "View Details",
                  style: TextStyle(
                    color: job.isSiteVisit
                        ? const Color(0xFF9333EA)
                        : colorPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// class JobCard extends StatelessWidget {
//   final String title;
//   final String client;
//   final String date;
//   final String amount;
//   final String payment;
//   final String status;
//
//   const JobCard({
//     super.key,
//     required this.title,
//     required this.client,
//     required this.date,
//     required this.amount,
//     required this.payment,
//     required this.status,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     Color statusColor = status == "In Progress" ? warningColor : colorPrimary;
//
//     return Container(
//       margin: const EdgeInsets.only(bottom: 15),
//       padding: const EdgeInsets.all(15),
//       decoration: BoxDecoration(
//         color: secondaryBackground,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(
//           color: strokeColor, // from your color file
//           width: 1,
//         ),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           /// TITLE + STATUS
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Text(
//                 title,
//                 style: const TextStyle(
//                   fontWeight: FontWeight.bold,
//                   fontSize: 15,
//                 ),
//               ),
//               Container(
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 10,
//                   vertical: 4,
//                 ),
//                 decoration: BoxDecoration(
//                   color: statusColor.withValues(alpha: 0.15),
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: Text(
//                   status,
//                   style: TextStyle(color: statusColor, fontSize: 12),
//                 ),
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 8),
//
//           Row(
//             spacing: 10,
//             children: [
//               Icon(Icons.perm_identity_rounded, color: primary),
//               Text(
//                 client,
//                 style: const TextStyle(fontSize: 13, color: Colors.grey),
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 4),
//
//           Row(
//             spacing: 10,
//             children: [
//               Icon(Icons.calendar_month, color: primary),
//               Text(
//                 date,
//                 style: const TextStyle(fontSize: 12, color: Colors.grey),
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 4),
//
//           Row(
//             spacing: 10,
//             children: [
//               Icon(Icons.currency_pound, color: primary),
//               Text(
//                 "$amount • $payment",
//                 style: const TextStyle(
//                   fontSize: 13,
//                   fontWeight: FontWeight.w500,
//                 ),
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 10),
//
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             decoration: BoxDecoration(
//               color: accent4,
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: const Center(
//               child: Text(
//                 "View Details",
//                 style: TextStyle(color: colorPrimary),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//

class DraftCard extends StatelessWidget {
  final HomeJobModel draft;
  final RxBool isLoading = false.obs;

  DraftCard({super.key, required this.draft});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor, width: 1),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // Left Status Accent Strip
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: Container(color: Colors.amber.shade600),
            ),
            Padding(
              padding: const EdgeInsets.only(
                left: 20,
                right: 16,
                top: 16,
                bottom: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title / Draft Label / Delete Icon Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          draft.title,
                          style: outfitBold(
                            fontSize: 16,
                            color: theme.MprimaryText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.amber.withValues(alpha: 0.12)
                              : Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isDark
                                ? Colors.amber.withValues(alpha: 0.25)
                                : Colors.amber.shade200,
                          ),
                        ),
                        child: Text(
                          "Draft",
                          style: outfitMedium(
                            fontSize: 11,
                            color: isDark
                                ? Colors.amber.shade400
                                : Colors.amber.shade800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () =>
                            Get.find<JobsController>().deleteDraft(draft),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.red.withValues(alpha: 0.1)
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.delete_outline,
                            color: Colors.red.shade400,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Customer metadata row
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        size: 15,
                        color: theme.MsecondaryText,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          draft.customerName,
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.MsecondaryText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Last edited metadata row
                  Row(
                    children: [
                      Icon(
                        Icons.edit_calendar_outlined,
                        size: 15,
                        color: theme.MsecondaryText,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Last edited: ${draft.updatedAt != null ? _formatSimpleDate(draft.updatedAt ?? DateTime.now()) : 'Unknown'}",
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Action Button
                  Row(
                    children: [
                      Expanded(
                        child: Obx(
                          () => SizedBox(
                            height: 38,
                            child: ElevatedButton.icon(
                              onPressed: isLoading.value
                                  ? null
                                  : () async {
                                      isLoading.value = true;
                                      try {
                                        // Initialize AddJobController with draft data
                                        Get.delete<AddJobController>();
                                        final addJobCtrl = Get.put(
                                          AddJobController(),
                                        );

                                        // We need the raw data from Firestore to load properly
                                        final draftDoc = await FirebaseFirestore
                                            .instance
                                            .collection('jobDrafts')
                                            .doc(draft.id)
                                            .get();

                                        if (draftDoc.exists) {
                                          addJobCtrl.loadFromDraft(
                                            draftDoc.data() ??
                                                <String, dynamic>{},
                                            draft.id,
                                            isDraft: true,
                                          );
                                          addJobCtrl.isLegacyPreview.value =
                                              true;
                                          Get.toNamed(Routes.addJob);
                                        }
                                      } catch (e) {
                                        // Ignore or handle error appropriately
                                      } finally {
                                        isLoading.value = false;
                                      }
                                    },
                              icon: isLoading.value
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.edit_note_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                              label: Text(
                                isLoading.value
                                    ? "Loading..."
                                    : "Continue Editing",
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: Colors.white,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatSimpleDate(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }
}
