import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/EditJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/task_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/widget/check_box.dart';
import 'package:day_done/widget/custom_button.dart';
import 'package:day_done/widget/custom_dropdown.dart';
import 'package:day_done/widget/custom_textform_field.dart';
import 'package:day_done/widget/key_board_disable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class EditJobScreen extends StatelessWidget {
  EditJobScreen({super.key});

  final controller = Get.put(EditJobController());

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return KeyBoardDisable(
      child: Scaffold(
        backgroundColor: theme.MprimaryBackground,
        appBar: AppBar(
          backgroundColor: theme.MprimaryBackground,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.MprimaryText),
            onPressed: () => Get.back(),
          ),
          centerTitle: true,
          title: Text(
            "Edit Job",
            style: AppStyle.tx16W500White.copyWith(
              fontSize: 20,
              color: theme.MprimaryText,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: Obx(
          () => controller.isLoading.value
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionLabel("Customer *", theme),
                                8.height,
                                CustomTextformField(
                                  readOnly: true,
                                  onTap: () {
                                    // showDialog(
                                    //   context: context,
                                    //   builder: (context) => SelectCustomerDialog(
                                    //     customers: controller.allCustomers,
                                    //     onSelect: (customer) {
                                    //       controller.selectedCustomerId = customer['id'];
                                    //       controller.customerController.text = customer['fullName'] ?? customer['name'] ?? '';
                                    //       controller.customerAddressController.text = customer['address'] ?? customer['customerAddress'] ?? '';
                                    //       controller.calculateTotals();
                                    //     },
                                    //   ),
                                    // );
                                  },
                                  controller: controller.customerController,
                                  hintText: "Select customer",
                                  prefix: Icon(
                                    Icons.person_outline,
                                    size: 20,
                                    color: theme.MsecondaryText,
                                  ),
                                  suffix: Icon(
                                    Icons.arrow_drop_down,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          12.width,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSectionLabel(
                                  "Address / Property *",
                                  theme,
                                ),
                                8.height,
                                Obx(() {
                                  if (controller.availableAddresses.length >
                                      1) {
                                    return CustomDropdownField(
                                      items: controller.availableAddresses,
                                      value: controller
                                          .customerAddressController
                                          .text,
                                      onChanged: (val) {
                                        if (val != null) {
                                          controller.selectAddress(val);
                                        }
                                      },
                                      hintText: "Select address",
                                      fillColor: theme.McardBackground,
                                    );
                                  }
                                  return CustomTextformField(
                                    readOnly: true,
                                    controller:
                                        controller.customerAddressController,
                                    hintText: "Enter address",
                                    prefix: Icon(
                                      Icons.location_on_outlined,
                                      size: 20,
                                      color: theme.MsecondaryText,
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                      5.height,
                      Text(
                        "Customer cannot be changed after job creation.",
                        style: outfitTextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                      16.height,
                      _buildSectionLabel("Job Reference *", theme),
                      8.height,
                      CustomTextformField(
                        readOnly: controller.isLocked,
                        controller: controller.jobIdController,
                        hintText: "Enter job reference",
                        prefix: Icon(
                          Icons.work_outline,
                          size: 20,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      Obx(
                        () => controller.jobsRequireWorkOrderNumbers.value
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  16.height,
                                  _buildSectionLabel(
                                    "Work Order Number",
                                    theme,
                                  ),
                                  8.height,
                                  CustomTextformField(
                                    readOnly: controller.isLocked,
                                    controller: controller.titleController,
                                    hintText:
                                        "Enter work order number (optional)",
                                    prefix: Icon(
                                      Icons.tag,
                                      size: 20,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(),
                      ),
                      24.height,
                      _buildSectionHeader("LINE ITEMS & PRICING", theme),
                      8.height,
                      Row(
                        children: [
                          GestureDetector(
                            onTap: controller.isLocked
                                ? null
                                : () => _showTemplatePicker(context, theme),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: controller.isLocked
                                    ? Colors.grey.withOpacity(0.05)
                                    : primary.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: controller.isLocked
                                      ? Colors.grey
                                      : primary,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.file_copy_outlined,
                                    size: 14,
                                    color: controller.isLocked
                                        ? Colors.grey
                                        : primary,
                                  ),
                                  8.width,
                                  Text(
                                    "Use Line Item Template",
                                    style: AppStyle.tx14W4001111.copyWith(
                                      fontSize: 12,
                                      color: controller.isLocked
                                          ? Colors.grey
                                          : primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      12.height,

                      Obx(
                        () => Column(
                          children: List.generate(
                            controller.tasks.length,
                            (index) => _LineItemWidget(
                              key: ValueKey(
                                'task_${controller.tasks[index].hashCode}_$index',
                              ),
                              index: index,
                              theme: theme,
                              controller: controller,
                            ),
                          ),
                        ),
                      ),
                      16.height,
                      Center(
                        child: GestureDetector(
                          onTap: controller.isLocked
                              ? null
                              : () => controller.addTask(),
                          child: Text(
                            "Add another task",
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 14,
                              color: controller.isLocked
                                  ? Colors.grey
                                  : primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      24.height,
                      _buildSectionHeader("TEAM", theme),
                      12.height,
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: theme.McardBackground,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              onTap: controller.isLocked
                                  ? null
                                  : () => controller.toggleAssignToMe(),
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: primary.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Obx(
                                      () => CustomCheckBox(
                                        isChecked: controller.isAssignedToMe,
                                        onTap: controller.isLocked
                                            ? null
                                            : () =>
                                                  controller.toggleAssignToMe(),
                                      ),
                                    ),
                                    12.width,
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "Assign to me",
                                            style: AppStyle.tx14W4001111
                                                .copyWith(
                                                  fontSize: 14,
                                                  color: theme.MprimaryText,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          Text(
                                            "Include myself in this job",
                                            style: AppStyle.tx14W4001111
                                                .copyWith(
                                                  fontSize: 12,
                                                  color: theme.MsecondaryText,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            12.height,
                            _buildSectionLabel("Select team members *", theme),
                            8.height,
                            GestureDetector(
                              onTap: controller.isLocked
                                  ? null
                                  : () => _showEmployeePicker(context, theme),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.McardBackground,
                                  border: Border.all(color: theme.MstrokeColor),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Obx(
                                        () => Text(
                                          controller.assignedEmployees.isEmpty
                                              ? "Select team members"
                                              : "${controller.assignedEmployees.length} member${controller.assignedEmployees.length > 1 ? 's' : ''} selected",
                                          style: AppStyle.tx14W4001111.copyWith(
                                            color:
                                                controller
                                                    .assignedEmployees
                                                    .isEmpty
                                                ? theme.MsecondaryText
                                                : theme.MprimaryText,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.people_outline,
                                      color: theme.MsecondaryText,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Obx(() {
                              if (controller.assignedEmployees.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: controller.assignedEmployees.map((
                                    empId,
                                  ) {
                                    final isMe =
                                        empId == controller.currentUserId;
                                    String name = "Unknown";
                                    if (isMe) {
                                      name =
                                          "${AppPreferences.getDisplayName() ?? 'Me'} (You)";
                                    } else {
                                      final emp = controller.allEmployees
                                          .firstWhere(
                                            (e) => e['id'] == empId,
                                            orElse: () => {},
                                          );
                                      name =
                                          emp['name'] ??
                                          emp['fullName'] ??
                                          'Unknown';
                                    }

                                    return Chip(
                                      label: Text(
                                        name,
                                        style: AppStyle.tx14W4001111.copyWith(
                                          fontSize: 11,
                                          color: primary,
                                        ),
                                      ),
                                      backgroundColor: primary.withOpacity(0.1),
                                      deleteIcon: controller.isLocked
                                          ? null
                                          : const Icon(
                                              Icons.close,
                                              size: 14,
                                              color: primary,
                                            ),
                                      onDeleted: controller.isLocked
                                          ? null
                                          : () => controller.assignedEmployees
                                                .remove(empId),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                        side: const BorderSide(color: primary),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 2,
                                      ),
                                      materialTapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    );
                                  }).toList(),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),

                      24.height,
                      _buildSectionHeader("SCHEDULE DETAILS", theme),
                      12.height,
                      // ── No date required checkbox ──
                      Obx(
                        () => Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              CustomCheckBox(
                                isChecked: controller.noDateRequired.value,
                                onTap: controller.isLocked
                                    ? null
                                    : () {
                                        controller.noDateRequired.value =
                                            !controller.noDateRequired.value;
                                        if (controller.noDateRequired.value) {
                                          // Clear date/time when no date selected
                                          controller.dateController.text = "";
                                          controller.timeController.text = "";
                                          controller.endTimeController.text =
                                              "";
                                          controller.noTimeRequired.value =
                                              false;
                                          controller.isRecurring.value = false;
                                        }
                                      },
                              ),
                              12.width,
                              Expanded(
                                child: Text(
                                  "No date required (job will be created as Waiting and won't go to calendar)",
                                  style: AppStyle.tx14W4001111.copyWith(
                                    fontSize: 13,
                                    color: theme.MprimaryText,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      8.height,
                      // ── Date / Time container — hidden when noDateRequired ──
                      Obx(
                        () => controller.noDateRequired.value
                            ? const SizedBox.shrink()
                            : Column(
                                children: [
                                  Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: theme.McardBackground,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: theme.MstrokeColor,
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: CustomTextformField(
                                                readOnly: true,
                                                onTap: controller.isLocked
                                                    ? null
                                                    : () =>
                                                          _selectDate(context),
                                                controller:
                                                    controller.dateController,
                                                label: "Date *",
                                                hintText: "Select date",
                                                suffix: Icon(
                                                  Icons.calendar_today_outlined,
                                                  size: 18,
                                                  color: theme.MsecondaryText,
                                                ),
                                              ),
                                            ),
                                            16.width,
                                            Obx(
                                              () => Row(
                                                children: [
                                                  CustomCheckBox(
                                                    isChecked: controller
                                                        .noTimeRequired
                                                        .value,
                                                    onTap: controller.isLocked
                                                        ? null
                                                        : () =>
                                                              controller
                                                                  .noTimeRequired
                                                                  .value = !controller
                                                                  .noTimeRequired
                                                                  .value,
                                                  ),
                                                  8.width,
                                                  Text(
                                                    "No time\nrequired",
                                                    style: AppStyle.tx14W4001111
                                                        .copyWith(
                                                          fontSize: 12,
                                                          color: theme
                                                              .MprimaryText,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        12.height,
                                        Obx(
                                          () => controller.noTimeRequired.value
                                              ? const SizedBox.shrink()
                                              : Column(
                                                  children: [
                                                    CustomTextformField(
                                                      readOnly: true,
                                                      onTap: controller.isLocked
                                                          ? null
                                                          : () => _selectTime(
                                                              context,
                                                              isStart: true,
                                                            ),
                                                      controller: controller
                                                          .timeController,
                                                      label:
                                                          "Time (24-hour format) *",
                                                      hintText: "Select time",
                                                      suffix: Icon(
                                                        Icons.access_time,
                                                        size: 18,
                                                        color: theme
                                                            .MsecondaryText,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Recurring Settings — hidden for published non-recurring jobs, read-only if recurring
                                  Obx(() {
                                    final isRec = controller.isRecurring.value;
                                    if (!isRec) {
                                      return const SizedBox.shrink();
                                    }

                                    return Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: theme.McardBackground,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: theme.MstrokeColor,
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(16),
                                      margin: const EdgeInsets.only(top: 12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if ((controller
                                                      .jobData
                                                      .value
                                                      ?.seriesId
                                                      .isNotEmpty ??
                                                  false) &&
                                              !controller.isLocked) ...[
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  "RECURRING SERIES",
                                                  style: AppStyle.tx14W4001111
                                                      .copyWith(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: primary,
                                                      ),
                                                ),
                                                GestureDetector(
                                                  onTap: () => controller
                                                      .stopRecurringSeries(),
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: errorRed
                                                          .withOpacity(0.1),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            4,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      "Stop Recurring",
                                                      style: AppStyle
                                                          .tx14W4001111
                                                          .copyWith(
                                                            fontSize: 10,
                                                            color: errorRed,
                                                            fontWeight:
                                                                FontWeight.bold,
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            12.height,
                                            const Divider(),
                                            12.height,
                                          ],
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.repeat,
                                                size: 20,
                                                color: theme.MprimaryText,
                                              ),
                                              8.width,
                                              Text(
                                                "Recurring Details",
                                                style: AppStyle.tx14W4001111
                                                    .copyWith(
                                                      fontSize: 14,
                                                      color: theme.MprimaryText,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                              ),
                                            ],
                                          ),
                                          16.height,
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      "REPEATS",
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color: theme
                                                            .MsecondaryText,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    4.height,
                                                    Text(
                                                      "Every ${controller.recurringInterval.value} ${controller.recurringFrequency.value}",
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color:
                                                            theme.MprimaryText,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      "START DATE",
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        color: theme
                                                            .MsecondaryText,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    4.height,
                                                    Text(
                                                      controller
                                                              .dateController
                                                              .text
                                                              .isNotEmpty
                                                          ? controller
                                                                .dateController
                                                                .text
                                                          : "—",
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color:
                                                            theme.MprimaryText,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (controller
                                                          .recurringEndCondition
                                                          .value ==
                                                      "On date" &&
                                                  controller
                                                          .recurringEndDate
                                                          .value !=
                                                      null)
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        "END DATE",
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: theme
                                                              .MsecondaryText,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                      4.height,
                                                      Text(
                                                        DateFormat(
                                                          'dd-MM-yyyy',
                                                        ).format(
                                                          controller
                                                              .recurringEndDate
                                                              .value!,
                                                        ),
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: theme
                                                              .MprimaryText,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                      ),
                      24.height,
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFEF3C7)),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Obx(
                              () => CustomCheckBox(
                                isChecked: controller.remindCustomer24h.value,
                                onTap: controller.isLocked
                                    ? null
                                    : () => controller.remindCustomer24h.value =
                                          !controller.remindCustomer24h.value,
                              ),
                            ),
                            12.width,
                            const Icon(
                              Icons.notifications_active_outlined,
                              color: Color(0xFFD97706),
                              size: 20,
                            ),
                            8.width,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Remind customer 24hrs before",
                                    style: AppStyle.tx14W4001111.copyWith(
                                      fontSize: 14,
                                      color: const Color(0xFF92400E),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    "Send the customer an automatic reminder notification 24 hours before this job is scheduled.",
                                    style: AppStyle.tx14W4001111.copyWith(
                                      fontSize: 11,
                                      color: const Color(0xFFB45309),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      24.height,
                      _buildSectionHeader("PRICING & PAYMENT", theme),
                      12.height,
                      Obx(() {
                        final status =
                            controller.jobData.value?.status ?? 'waiting';
                        final canSendQuote =
                            status == 'waiting' || status == 'cancelled';

                        return Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: canSendQuote
                                ? const Color(0xFFF0F7FF)
                                : theme.McardBackground.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: canSendQuote
                                  ? const Color(0xFFD0E7FF)
                                  : theme.MstrokeColor,
                            ),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CustomCheckBox(
                                    isChecked: controller.sendQuote.value,
                                    onTap:
                                        (canSendQuote && !controller.isLocked)
                                        ? () => controller.sendQuote.value =
                                              !controller.sendQuote.value
                                        : null,
                                  ),
                                  12.width,
                                  const Icon(
                                    Icons.description_outlined,
                                    color: Color(0xFF1E5DE7),
                                    size: 20,
                                  ),
                                  8.width,
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Send quotation",
                                          style: AppStyle.tx14W4001111.copyWith(
                                            fontSize: 14,
                                            color: const Color(0xFF1E3A8A),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          "Job will be scheduled after customer approves the quotation.",
                                          style: AppStyle.tx14W4001111.copyWith(
                                            fontSize: 11,
                                            color: const Color(0xFF1E40AF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (!canSendQuote) ...[
                                8.height,
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.info_outline,
                                      size: 14,
                                      color: Colors.orange,
                                    ),
                                    8.width,
                                    Expanded(
                                      child: Text(
                                        "Quote sending is available when a job is in Waiting or Cancelled status.",
                                        style: AppStyle.tx14W4001111.copyWith(
                                          fontSize: 11,
                                          color: Colors.orange.shade800,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                      12.height,
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: theme.McardBackground,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Obx(() {
                              final status =
                                  controller.jobData.value?.status
                                      .toLowerCase() ??
                                  'created';
                              final isLocked = status != 'created';

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CustomDropdownField(
                                    label: "Payment Terms *",
                                    hintText: "Select Payment Term",
                                    items: const [
                                      "due_on_completion",
                                      "deposit_10",
                                      "deposit_50",
                                      "custom",
                                    ],
                                    itemLabelBuilder: (val) {
                                      switch (val) {
                                        case 'deposit_10':
                                          return "10% Advance, 90% on Completion";
                                        case 'deposit_50':
                                          return "50% Advance, 50% on Completion";
                                        case 'custom':
                                          return "Custom";
                                        default:
                                          return "Due on Completion";
                                      }
                                    },
                                    value:
                                        const [
                                          "due_on_completion",
                                          "deposit_10",
                                          "deposit_50",
                                          "custom",
                                        ].contains(
                                          controller.paymentTerms.value,
                                        )
                                        ? controller.paymentTerms.value
                                        : null,
                                    onChanged: isLocked
                                        ? null
                                        : (val) =>
                                              controller.paymentTerms.value =
                                                  val ?? "due_on_completion",
                                  ),
                                  if (controller.paymentTerms.value ==
                                      'custom') ...[
                                    16.height,
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Deposit ${controller.customDepositPercentage.value}%',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                        Text(
                                          'Outstanding ${100 - controller.customDepositPercentage.value}%',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SliderTheme(
                                      data: SliderThemeData(
                                        trackHeight: 4,
                                        activeTrackColor: primary,
                                        inactiveTrackColor: theme.MstrokeColor,
                                        thumbColor: primary,
                                      ),
                                      child: Slider(
                                        value: controller
                                            .customDepositPercentage
                                            .value
                                            .toDouble(),
                                        min: 5,
                                        max: 95,
                                        divisions: 18,
                                        onChanged: isLocked
                                            ? null
                                            : (val) {
                                                controller
                                                    .customDepositPercentage
                                                    .value = val
                                                    .toInt();
                                              },
                                      ),
                                    ),
                                    Text(
                                      '${controller.customDepositPercentage.value}% deposit, ${100 - controller.customDepositPercentage.value}% due on completion',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                  if (isLocked) ...[
                                    6.height,
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.info_outline,
                                          size: 13,
                                          color: Colors.orange,
                                        ),
                                        6.width,
                                        Expanded(
                                          child: Text(
                                            "Payment terms cannot be changed after job creation.",
                                            style: AppStyle.tx14W4001111
                                                .copyWith(
                                                  fontSize: 11,
                                                  color: Colors.orange.shade800,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              );
                            }),
                            16.height,
                            _buildSectionLabel("Payment Methods", theme),
                            8.height,
                            Obx(
                              () => Wrap(
                                spacing: 8,
                                children:
                                    [
                                      {
                                        'id': 'bank_transfer',
                                        'label': 'Bank Transfer',
                                      },
                                      {'id': 'cash', 'label': 'Cash'},
                                      {
                                        'id': 'online_payment',
                                        'label': 'Online Payment',
                                      },
                                    ].map((method) {
                                      bool selected = controller
                                          .allowedPaymentMethods
                                          .contains(method['id']);
                                      return GestureDetector(
                                        onTap: controller.isLocked
                                            ? null
                                            : () => controller
                                                  .togglePaymentMethod(
                                                    method['id']!,
                                                  ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? Colors.green.withOpacity(0.1)
                                                : theme.MsecondaryBackground,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: selected
                                                  ? Colors.green
                                                  : theme.MstrokeColor,
                                            ),
                                          ),
                                          child: Text(
                                            method['label']!,
                                            style: AppStyle.tx14W4001111
                                                .copyWith(
                                                  fontSize: 12,
                                                  color: selected
                                                      ? Colors.green
                                                      : theme.MprimaryText,
                                                  fontWeight: selected
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      24.height,
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: theme.isDarkMode
                              ? Colors.blue.withOpacity(0.1)
                              : const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Estimated Total",
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                                fontSize: 16,
                              ),
                            ),
                            Obx(
                              () => Text(
                                "£${controller.totalAmount.value.toStringAsFixed(2)}",
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: const Color(0xFF1E5DE7),
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      24.height,
                      _buildSectionHeader("TAGS & NOTES", theme),
                      12.height,
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: theme.McardBackground,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            CustomTextformField(
                              readOnly: controller.isLocked,
                              controller: controller.descriptionController,
                              maxLines: 3,
                              label: "Description",
                              hintText: "Write description...",
                            ),
                            16.height,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CustomTextformField(
                                  readOnly: controller.isLocked,
                                  controller: controller.tagInputController,
                                  label: "Tags",
                                  hintText: controller.isLocked
                                      ? "Locked"
                                      : "Type a tag and press Enter",
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: controller.isLocked
                                      ? null
                                      : (val) => controller.addTag(val),
                                  prefix: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Icon(
                                      Icons.local_offer_outlined,
                                      color: theme.MsecondaryText,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                8.height,
                                Obx(
                                  () => Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: controller.jobTags.map((tag) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: primary.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: primary.withOpacity(0.3),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              tag,
                                              style: AppStyle.tx14W4001111
                                                  .copyWith(
                                                    color: primary,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                            ),
                                            8.width,
                                            GestureDetector(
                                              onTap: controller.isLocked
                                                  ? null
                                                  : () => controller.removeTag(
                                                      tag,
                                                    ),
                                              child: const Icon(
                                                Icons.close,
                                                size: 14,
                                                color: primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              ],
                            ),
                            16.height,
                            CustomTextformField(
                              readOnly: controller.isLocked,
                              controller: controller.internalNotesController,
                              maxLines: 3,
                              label: "Internal Notes",
                              hintText:
                                  "Notes for team members (not visible to customer)",
                            ),
                            16.height,
                            CustomTextformField(
                              readOnly: controller.isLocked,
                              controller: controller.customerNotesController,
                              maxLines: 3,
                              label: "Customer Notes",
                              hintText: "Notes visible to customer",
                            ),
                          ],
                        ),
                      ),
                      40.height,
                      CustomButton(
                        borderRadius: BorderRadius.circular(16),
                        text: "Save Changes",
                        onTap: controller.isLocked
                            ? null
                            : () => controller.updateJob(),
                        height: 52,
                        isLoading: controller.isLoading.value,
                        colors: controller.isLocked
                            ? const [Colors.grey, Colors.grey]
                            : const [Color(0xFF58ACFE), Color(0xFF1E5DE7)],
                      ),
                      16.height,
                      CustomButton(
                        borderRadius: BorderRadius.circular(16),
                        text: "Cancel",
                        onTap: () => Get.back(),
                        textColor: primary,
                        boxColor: theme.isDarkMode
                            ? darkSecondaryBackground
                            : accent4,
                        height: 52,
                      ),
                      // 16.height,
                      // CustomButton(
                      //   borderRadius: BorderRadius.circular(16),
                      //   text: "Delete Job",
                      //   onTap: () => controller.deleteJob(),
                      //   textColor: Colors.red,
                      //   boxColor: Colors.red.withOpacity(0.1),
                      //   height: 52,
                      // ),
                      30.height,
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, ThemeConfig theme) {
    return Text(
      title,
      style: AppStyle.tx14W4001111.copyWith(
        fontSize: 12,
        color: theme.MsecondaryText,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.1,
      ),
    );
  }

  Widget _buildSectionLabel(String text, ThemeConfig theme) {
    return Text(
      text,
      style: AppStyle.tx14W4001111.copyWith(
        color: theme.MprimaryText,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  void _showEmployeePicker(BuildContext context, ThemeConfig theme) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.3,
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
              Text(
                "Assign Team Members",
                style: AppStyle.tx16W500White.copyWith(
                  color: theme.MprimaryText,
                ),
              ),
              16.height,
              Expanded(
                child: Obx(
                  () => ListView.builder(
                    controller: scrollController,
                    itemCount: controller.allEmployees.length,
                    itemBuilder: (context, index) {
                      var emp = controller.allEmployees[index];
                      var empId = emp['id'] as String;
                      if (emp['email'] == AppPreferences.getEmail()) {
                        return Container();
                      }
                      return Obx(
                        () => CheckboxListTile(
                          title: Text(
                            emp['name'] ?? emp['fullName'] ?? "Unknown",
                          ),
                          value: controller.assignedEmployees.contains(empId),
                          activeColor: primary,
                          onChanged: (val) {
                            if (val == true) {
                              controller.assignedEmployees.add(empId);
                            } else {
                              controller.assignedEmployees.remove(empId);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
              20.height,
              SafeArea(
                top: false,
                child: CustomButton(
                  text: "Done",
                  onTap: () => Navigator.of(ctx).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTemplatePicker(BuildContext context, ThemeConfig theme) {
    String searchQuery = '';
    String selectedCategory = 'All Categories';
    final Set<String> selectedTemplateIds = {};

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final templates = controller.taskTemplates;

          final Set<String> categorySet = {'All Categories'};
          for (var t in templates) {
            final cat = (t['category'] ?? '').toString().trim();
            if (cat.isNotEmpty) categorySet.add(cat);
          }
          final categories = categorySet.toList();

          final filtered = templates.where((t) {
            final name = (t['name'] ?? '').toString().toLowerCase();
            final desc = (t['description'] ?? '').toString().toLowerCase();
            final cat = (t['category'] ?? '').toString();
            final q = searchQuery.toLowerCase();

            final matchesSearch =
                q.isEmpty || name.contains(q) || desc.contains(q);
            final matchesCat =
                selectedCategory == 'All Categories' || cat == selectedCategory;
            return matchesSearch && matchesCat;
          }).toList();

          return Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 40,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: theme.McardBackground,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 12, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Line Item Templates',
                              style: AppStyle.tx16W500White.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            4.height,
                            Text(
                              selectedTemplateIds.isEmpty
                                  ? 'Choose pre-built line items to add to your job'
                                  : '${selectedTemplateIds.length} template${selectedTemplateIds.length == 1 ? '' : 's'} selected',
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: Icon(Icons.close, color: theme.MsecondaryText),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    onChanged: (v) => setDialogState(() => searchQuery = v),
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MprimaryText,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search templates by name or description...',
                      hintStyle: AppStyle.tx14W4001111.copyWith(
                        color: theme.MsecondaryText,
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: theme.MsecondaryText,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: theme.McardBackground,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: primary,
                          width: 1.5,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_offer_outlined,
                        color: theme.MsecondaryText,
                        size: 18,
                      ),
                      8.width,
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedCategory,
                          isExpanded: true,
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: primary,
                                width: 1.5,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: primary,
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          items: categories
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(
                                    c,
                                    style: AppStyle.tx14W4001111.copyWith(
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setDialogState(
                            () => selectedCategory = v ?? 'All Categories',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: RichText(
                    text: TextSpan(
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MsecondaryText,
                        fontSize: 12,
                      ),
                      children: [
                        const TextSpan(text: 'Total: '),
                        TextSpan(
                          text: '${templates.length}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const TextSpan(text: '   Showing: '),
                        TextSpan(
                          text: '${filtered.length}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: controller.isLoading.value && templates.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'No templates found.',
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemBuilder: (_, i) {
                            final t = filtered[i];
                            final tid = t['id'] as String? ?? i.toString();
                            final tname = (t['name'] ?? '').toString().trim();
                            final isSelected = selectedTemplateIds.contains(
                              tid,
                            );

                            final rawTags = t['tags'];
                            final List<String> tags = rawTags is List
                                ? rawTags.map((e) => e.toString()).toList()
                                : rawTags is String && rawTags.isNotEmpty
                                ? [rawTags]
                                : [];

                            return GestureDetector(
                              onTap: () => setDialogState(() {
                                if (isSelected) {
                                  selectedTemplateIds.remove(tid);
                                } else {
                                  selectedTemplateIds.add(tid);
                                }
                              }),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? primary.withOpacity(0.05)
                                      : theme.McardBackground,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? primary
                                        : theme.MstrokeColor,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  tname,
                                                  style: AppStyle.tx14W4001111
                                                      .copyWith(
                                                        color:
                                                            theme.MprimaryText,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                              if (t['price'] != null)
                                                Container(
                                                  margin: const EdgeInsets.only(
                                                    left: 8,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFDCFCE7,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          6,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    '£${(t['price'] as num).toStringAsFixed(2)}',
                                                    style: const TextStyle(
                                                      color: Color(0xFF16A34A),
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if ((t['description'] ?? '')
                                              .toString()
                                              .isNotEmpty) ...[
                                            4.height,
                                            Text(
                                              t['description'].toString(),
                                              style: AppStyle.tx14W4001111
                                                  .copyWith(
                                                    color: theme.MsecondaryText,
                                                    fontSize: 12,
                                                  ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                          if (tags.isNotEmpty) ...[
                                            6.height,
                                            Wrap(
                                              spacing: 6,
                                              children: tags
                                                  .map(
                                                    (tag) => Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                            vertical: 3,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: theme
                                                            .MsecondaryBackground,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        tag,
                                                        style: AppStyle
                                                            .tx14W4001111
                                                            .copyWith(
                                                              fontSize: 11,
                                                              color: theme
                                                                  .MsecondaryText,
                                                            ),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    8.width,
                                    if (isSelected)
                                      Icon(
                                        Icons.check_circle,
                                        color: primary,
                                        size: 22,
                                      )
                                    else
                                      Icon(
                                        Icons.circle_outlined,
                                        color: Colors.grey.shade300,
                                        size: 22,
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            side: BorderSide(color: theme.MstrokeColor),
                          ),
                          child: Text(
                            'Cancel',
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      16.width,
                      Expanded(
                        child: ElevatedButton(
                          onPressed: selectedTemplateIds.isEmpty
                              ? null
                              : () {
                                  for (final id in selectedTemplateIds) {
                                    final selected = filtered.firstWhere(
                                      (t) => (t['id'] ?? '') == id,
                                      orElse: () => {},
                                    );
                                    if (selected.isEmpty) continue;

                                    controller.tasks.add(
                                      JobTask(
                                        name: selected['name'] ?? '',
                                        description:
                                            selected['description'] ?? '',
                                        price: (selected['price'] ?? 0.0)
                                            .toDouble(),
                                        quantity: 1,
                                        vatRate: controller.vatRate.value,
                                      ),
                                    );
                                  }

                                  if (controller.tasks.length > 1 &&
                                      controller.tasks[0].name.isEmpty &&
                                      controller.tasks[0].price == 0) {
                                    controller.tasks.removeAt(0);
                                  }

                                  controller.calculateTotals();
                                  Navigator.of(ctx).pop();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedTemplateIds.isEmpty
                                ? theme.MsecondaryBackground
                                : primary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            selectedTemplateIds.isEmpty
                                ? 'Add Templates'
                                : 'Add ${selectedTemplateIds.length} Template${selectedTemplateIds.length == 1 ? '' : 's'}',
                            style: AppStyle.tx14W4001111.copyWith(
                              color: selectedTemplateIds.isEmpty
                                  ? theme.MsecondaryText
                                  : Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    DateTime initial = DateTime.now();
    while (controller.isDateHoliday(initial)) {
      initial = initial.add(const Duration(days: 1));
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      selectableDayPredicate: (DateTime val) => !controller.isDateHoliday(val),
    );
    if (picked != null) {
      controller.dateController.text = DateFormat('dd-MM-yyyy').format(picked);
    }
  }

  Future<void> _selectTime(BuildContext context, {bool isStart = true}) async {
    final theme = ThemeConfig(context);
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        final colorScheme = theme.isDarkMode
            ? ColorScheme.dark(
                primary: primary,
                onPrimary: Colors.white,
                secondary: primary,
                onSecondary: Colors.white,
                surface: theme.McardBackground,
                onSurface: theme.MprimaryText,
              )
            : ColorScheme.light(
                primary: primary,
                onPrimary: Colors.white,
                secondary: primary,
                onSecondary: Colors.white,
                surface: Colors.white,
                onSurface: theme.MprimaryText,
              );

        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: colorScheme,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: primary),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: theme.McardBackground,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: theme.McardBackground,
              dayPeriodColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return primary;
                }
                return Colors.transparent;
              }),
              dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return theme.MprimaryText;
              }),
              dayPeriodBorderSide: const BorderSide(color: primary),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      String formatted =
          "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";
      if (isStart) {
        controller.timeController.text = formatted;
        controller.noTimeRequired.value = false;
      } else {
        controller.endTimeController.text = formatted;
      }
    }
  }
}

class _LineItemWidget extends StatefulWidget {
  final int index;
  final ThemeConfig theme;
  final EditJobController controller;
  const _LineItemWidget({
    super.key,
    required this.index,
    required this.theme,
    required this.controller,
  });
  @override
  State<_LineItemWidget> createState() => _LineItemWidgetState();
}

class _LineItemWidgetState extends State<_LineItemWidget> {
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _qtyCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _vatRateCtrl;
  Worker? _vatRateWorker;
  late bool _usesDefaultVatRate;
  bool _applyingDefaultVatRate = false;
  EditJobController get ctrl => widget.controller;
  ThemeConfig get theme => widget.theme;
  int get index => widget.index;

  @override
  void initState() {
    super.initState();
    final task = ctrl.tasks[index];
    _nameCtrl = TextEditingController(text: task.name);
    _descCtrl = TextEditingController(text: task.description);
    _qtyCtrl = TextEditingController(text: task.quantity.toString());
    _priceCtrl = TextEditingController(text: task.price.toStringAsFixed(2));
    _usesDefaultVatRate = task.vatRate == null;
    final initialVatRate = task.vatRate ?? ctrl.vatRate.value;
    _vatRateCtrl = TextEditingController(text: initialVatRate.toString());
    _nameCtrl.addListener(_syncName);
    _descCtrl.addListener(_syncDesc);
    _qtyCtrl.addListener(_syncQty);
    _priceCtrl.addListener(_syncPrice);
    _vatRateCtrl.addListener(_syncVatRate);
    _vatRateWorker = ever<double>(ctrl.vatRate, _applyDefaultVatRate);
    _applyDefaultVatRate(initialVatRate);
  }

  void _applyDefaultVatRate(double rate) {
    if (!_usesDefaultVatRate || index >= ctrl.tasks.length) return;
    _applyingDefaultVatRate = true;
    _vatRateCtrl.text = rate.toString();
    _applyingDefaultVatRate = false;
    ctrl.tasks[index].vatRate = rate;
    ctrl.calculateTotals();
  }

  void _syncName() {
    if (index < ctrl.tasks.length) ctrl.tasks[index].name = _nameCtrl.text;
  }

  void _syncDesc() {
    if (index < ctrl.tasks.length) {
      ctrl.tasks[index].description = _descCtrl.text;
    }
  }

  void _syncQty() {
    if (index < ctrl.tasks.length) {
      ctrl.tasks[index].quantity = double.tryParse(_qtyCtrl.text) ?? 1.0;
      ctrl.calculateTotals();
      if (mounted) setState(() {});
    }
  }

  void _syncPrice() {
    if (index < ctrl.tasks.length) {
      ctrl.tasks[index].price = double.tryParse(_priceCtrl.text) ?? 0.0;
      ctrl.calculateTotals();
      if (mounted) setState(() {});
    }
  }

  void _syncVatRate() {
    if (index < ctrl.tasks.length) {
      if (!_applyingDefaultVatRate) _usesDefaultVatRate = false;
      ctrl.tasks[index].vatRate = double.tryParse(_vatRateCtrl.text) ?? 0.0;
      ctrl.calculateTotals();
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_syncName);
    _descCtrl.removeListener(_syncDesc);
    _qtyCtrl.removeListener(_syncQty);
    _priceCtrl.removeListener(_syncPrice);
    _vatRateCtrl.removeListener(_syncVatRate);
    _vatRateWorker?.dispose();
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _vatRateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (index >= ctrl.tasks.length) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Line Item #${index + 1}",
                  style: AppStyle.tx14W4001111.copyWith(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
                if (ctrl.tasks.length > 1)
                  GestureDetector(
                    onTap: ctrl.isLocked ? null : () => ctrl.removeTask(index),
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: ctrl.isLocked ? theme.MsecondaryText : errorRed,
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Line Item Name",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MprimaryText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                4.height,
                TextField(
                  readOnly: ctrl.isLocked,
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    hintText: "e.g., Fit Socket",
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                8.height,
                Text(
                  "Description (Optional)",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MsecondaryText,
                    fontSize: 12,
                  ),
                ),
                4.height,
                TextField(
                  readOnly: ctrl.isLocked,
                  controller: _descCtrl,
                  maxLines: null,
                  style: AppStyle.tx14W4001111.copyWith(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: "Additional details for the quote...",
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                12.height,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Qty",
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          4.height,
                          TextField(
                            readOnly: ctrl.isLocked,
                            controller: _qtyCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    12.width,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Obx(
                            () => Text(
                              "Unit Price${ctrl.vatEnabled.value ? (ctrl.pricesIncludeVAT.value ? " (inc VAT)" : " (ex VAT)") : ""}",
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          4.height,
                          TextField(
                            readOnly: ctrl.isLocked,
                            controller: _priceCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            decoration: InputDecoration(
                              prefixText: "£ ",
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    12.width,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Line Total",
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          4.height,
                          Obx(() {
                            if (index >= ctrl.tasks.length) {
                              return const SizedBox(height: 48);
                            }
                            final t = ctrl.tasks[index];
                            return Container(
                              height: 48,
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.MstrokeColor),
                                color: theme.McardBackground.withOpacity(0.5),
                              ),
                              child: Text(
                                "£${t.lineTotal.toStringAsFixed(2)}",
                                style: AppStyle.tx14W4001111.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.MprimaryText,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
                Obx(
                  () => ctrl.vatEnabled.value
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            12.height,
                            Text(
                              ctrl.customerVatExempt.value
                                  ? "VAT Rate (%) - VAT Exempt"
                                  : "VAT Rate (%)",
                              style: AppStyle.tx14W4001111.copyWith(
                                color: ctrl.customerVatExempt.value
                                    ? Colors.orange
                                    : theme.MprimaryText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            4.height,
                            TextField(
                              controller: ctrl.customerVatExempt.value
                                  ? TextEditingController(text: "0")
                                  : _vatRateCtrl,
                              enabled:
                                  !ctrl.customerVatExempt.value &&
                                  !ctrl.isLocked,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d*'),
                                ),
                              ],
                              decoration: InputDecoration(
                                hintText: ctrl.vatRate.value.toString(),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                disabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide(
                                    color: Colors.orange.withOpacity(0.5),
                                  ),
                                ),
                                fillColor: ctrl.customerVatExempt.value
                                    ? Colors.orange.withOpacity(0.05)
                                    : null,
                                filled: ctrl.customerVatExempt.value,
                              ),
                            ),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
                16.height,
                Row(
                  children: [
                    CustomCheckBox(
                      isChecked: ctrl.tasks[index].isMandatory,
                      onTap: ctrl.isLocked
                          ? null
                          : () {
                              ctrl.tasks[index].isMandatory =
                                  !ctrl.tasks[index].isMandatory;
                              if (mounted) setState(() {});
                            },
                    ),
                    8.width,
                    Text(
                      "Make Line Item Mandatory",
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
