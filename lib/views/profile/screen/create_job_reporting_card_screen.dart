import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/create_job_reporting_card_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class CreateJobReportingCardScreen extends StatelessWidget {
  const CreateJobReportingCardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final ctrl = Get.find<CreateJobReportingCardController>();

    final customerNames = [
      if (ctrl.initialJob != null) ctrl.initialJob!.customerName,
      ...ctrl.engineerNames,
    ].join(' • ');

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
          onPressed: Get.back,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Job Reporting Card Details',
              style: outfitMedium(fontSize: 18, color: theme.titleColor),
            ),
            if (customerNames.isNotEmpty)
              Text(
                customerNames,
                style: outfitRegular(fontSize: 12, color: theme.bodyColor),
              ),
          ],
        ),
        centerTitle: false,
      ),
      body: Form(
        key: ctrl.formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Column(
                      children: [
                        _buildGrid(context, [
                          _FormField(
                            label: 'Unique Job Number',
                            hint: 'e.g. KASH003',
                            controller: ctrl.uniqueJobNumberCtrl,
                            theme: theme,
                            required: true,
                          ),
                          _FormField(
                            label: 'Customer Name',
                            hint: 'Enter customer name',
                            controller: ctrl.customerNameCtrl,
                            theme: theme,
                            required: true,
                          ),
                          _FormField(
                            label: 'Client Name',
                            hint: 'e.g. ABC Fleet Services Ltd',
                            controller: ctrl.clientNameCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Clients Job Number',
                            hint: 'e.g. CL-28741',
                            controller: ctrl.clientsJobNumberCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Clients Reference Number',
                            hint: 'e.g. REF-5928',
                            controller: ctrl.clientsReferenceNumberCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Job Type',
                            hint: 'e.g. Vehicle tracker installation',
                            controller: ctrl.jobTypeCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Job Postcode',
                            hint: 'e.g. SW19 3TB',
                            controller: ctrl.jobPostcodeCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Vehicle Registration',
                            hint: 'e.g. AB12 CDE',
                            controller: ctrl.vehicleRegistrationCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Vehicle Make',
                            hint: 'e.g. Ford',
                            controller: ctrl.vehicleMakeCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Vehicle Model',
                            hint: 'e.g. Transit Custom',
                            controller: ctrl.vehicleModelCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'PO Number',
                            hint: 'e.g. PO-18420',
                            controller: ctrl.poNumberCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Invoice Number',
                            hint: 'e.g. INV-10045',
                            controller: ctrl.invoiceNumberCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Job Proof Code',
                            hint: 'e.g. JP-4921',
                            controller: ctrl.jobProofCodeCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Device Serial Number',
                            hint: 'e.g. SN123456789',
                            controller: ctrl.deviceSerialNumberCtrl,
                            theme: theme,
                          ),
                          _FormField(
                            label: 'Device IMEI Number',
                            hint: 'e.g. 356938035643809',
                            controller: ctrl.deviceImeiNumberCtrl,
                            theme: theme,
                          ),
                          _buildDatePicker(ctrl, theme, context),
                          _FormField(
                            label: 'Job Price',
                            hint: 'e.g. 150.00',
                            controller: ctrl.jobPriceCtrl,
                            theme: theme,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                          _buildSwitchField(
                            'Did The Job Complete',
                            ctrl.didTheJobComplete,
                            theme,
                          ),
                          _buildSwitchField(
                            'Did The Job Get Cancelled',
                            ctrl.didTheJobGetCancelled,
                            theme,
                          ),
                          _buildSwitchField(
                            'Did The Job Get Invoiced',
                            ctrl.didTheJobGetInvoiced,
                            theme,
                          ),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _buildBottomNav(ctrl, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildGrid(BuildContext context, List<Widget> children) {
    // For mobile we stack them, for larger screens we can use a grid
    final isWide = MediaQuery.of(context).size.width > 600;
    if (isWide) {
      return GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 3.5,
        children: children,
      );
    }

    return Column(
      children: children
          .map(
            (c) =>
                Padding(padding: const EdgeInsets.only(bottom: 16), child: c),
          )
          .toList(),
    );
  }

  Widget _buildDatePicker(
    CreateJobReportingCardController ctrl,
    ThemeConfig theme,
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Job Date',
          style: outfitMedium(fontSize: 13, color: theme.bodyColor),
        ),
        const SizedBox(height: 6),
        Obx(() {
          return GestureDetector(
            onTap: () => ctrl.pickJobDate(context),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: theme.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: ctrl.jobDate.value != null
                      ? primary
                      : theme.dividerColor,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: ctrl.jobDate.value != null
                        ? primary
                        : theme.bodyColor,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    ctrl.jobDate.value != null
                        ? DateFormat(
                            'EEEE, d MMMM yyyy',
                          ).format(ctrl.jobDate.value!)
                        : 'Select job date',
                    style: outfitRegular(
                      fontSize: 14,
                      color: ctrl.jobDate.value != null
                          ? theme.titleColor
                          : theme.bodyColor,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: theme.bodyColor,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSwitchField(String label, RxBool rxBool, ThemeConfig theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: outfitMedium(fontSize: 13, color: theme.bodyColor),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Obx(
          () => Container(
            height: 48,
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      rxBool.value ? 'Yes' : 'No',
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.titleColor,
                      ),
                    ),
                  ),
                ),
                Switch(
                  value: rxBool.value,
                  onChanged: (v) => rxBool.value = v,
                  activeThumbColor: primary,
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav(
    CreateJobReportingCardController ctrl,
    ThemeConfig theme,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Obx(() {
        final saving = ctrl.isSaving.value;
        return Row(
          children: [
            OutlinedButton(
              onPressed: saving ? null : Get.back,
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
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: saving ? null : () => ctrl.saveCard(asDraft: true),
                icon: Icon(
                  Icons.save_outlined,
                  size: 16,
                  color: theme.titleColor,
                ),
                label: Text(
                  'Save Draft',
                  style: outfitMedium(fontSize: 13, color: theme.titleColor),
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: theme.dividerColor),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: saving
                    ? null
                    : () => ctrl.saveCard(asDraft: false),
                icon: const Icon(Icons.send, size: 16, color: Colors.white),
                label: Text(
                  ctrl.editCardId != null
                      ? 'Update Job Card'
                      : 'Save Job Card',
                  style: outfitMedium(fontSize: 13, color: Colors.white),
                  overflow: TextOverflow.ellipsis,
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        );

      }),
    );
  }
}

class _FormField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final ThemeConfig theme;
  final bool required;
  final TextInputType keyboardType;

  const _FormField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.theme,
    this.required = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: outfitMedium(fontSize: 13, color: theme.bodyColor),
            ),
            if (required)
              Text(
                ' *',
                style: outfitMedium(
                  fontSize: 13,
                  color: const Color(0xFFDC2626),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 48,
          child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            style: outfitRegular(fontSize: 14, color: theme.titleColor),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: outfitRegular(fontSize: 13, color: theme.bodyColor),
              filled: true,
              fillColor: theme.cardBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 0,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.dividerColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primary, width: 1.5),
              ),
            ),
            validator: required
                ? (v) =>
                      (v == null || v.trim().isEmpty) ? '$label required' : null
                : null,
          ),
        ),
      ],
    );
  }
}
